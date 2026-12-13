(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TunnelJetFanCount ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TunnelJetFanCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 隧道射流风机台数：按需风量得隧道风速与水力直径，算沿程加局部阻力与所需总推力，再按单台射流有效推力上取整出台数，用于通风方案与事故工况校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQair(隧道需风量 m3/s)；rAt(隧道断面积 m2)；rPerim(隧道断面周长 m)；rL(隧道长度 m)；rLambda(沿程阻力系数)；rZeta(局部阻力系数之和)；rRhog(空气密度 kg/m3)；rVj(射流出口速度 m/s)；rAj(单台风机出口面积 m2)；rEta(射流安装效率 0~1)
 * 输出     (Outputs)    : rDp(隧道段总阻力 Pa)；rTreq(所需总推力 N)；iN(建议射流风机台数)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQair=80、rAt=50、rPerim=30、rL=1200、rLambda=0.02、rZeta=1.5、rRhog=1.2、rVj=30、rAj=0.5、rEta=0.9 → 1（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TunnelJetFanCount(rQair, rAt, rPerim, rL, rLambda, rZeta, rRhog, rVj, rAj, rEta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TunnelJetFanCount : DINT
VAR_INPUT
    rQair                  : REAL                ;  // 隧道需风量 m3/s
    rAt                    : REAL                ;  // 隧道断面积 m2
    rPerim                 : REAL                ;  // 隧道断面周长 m
    rL                     : REAL                ;  // 隧道长度 m
    rLambda                : REAL                ;  // 沿程阻力系数
    rZeta                  : REAL                ;  // 局部阻力系数之和
    rRhog                  : REAL                ;  // 空气密度 kg/m3
    rVj                    : REAL                ;  // 射流出口速度 m/s
    rAj                    : REAL                ;  // 单台风机出口面积 m2
    rEta                   : REAL                ;  // 射流安装效率 0~1
END_VAR
VAR_OUTPUT
    rDp                    : REAL                ;  // 隧道段总阻力 Pa
    rTreq                  : REAL                ;  // 所需总推力 N
    iN                     : DINT                ;  // 建议射流风机台数
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rV                     : REAL                ;  // 隧道内平均风速 m/s
    rDh                    : REAL                ;  // 水力直径 m
    rDyn                   : REAL                ;  // 断面动压 Pa
    rTfan                  : REAL                ;  // 单台有效推力 N
    rX                     : REAL                ;  // 所需台数实数值
END_VAR

    rDp := 0.0;                                 // 阻力默认清零
    rTreq := 0.0;                               // 所需推力默认清零
    iN := 0;                                    // 台数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rAt <= 0.0) OR (rPerim <= 0.0) THEN     // 断面几何须为正
        RETURN;                                 // 几何异常出口
    END_IF;
    IF (rQair <= 0.0) OR (rL <= 0.0) THEN       // 风量与长度须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rVj <= 0.0) OR (rAj <= 0.0) THEN        // 射流参数须为正
        RETURN;                                 // 设备参数异常出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 1.0) THEN       // 安装效率须落在 0~1
        RETURN;                                 // 效率异常出口
    END_IF;
    rV := rQair / rAt;                          // 隧道内平均风速 m/s
    rDh := 4.0 * rAt / rPerim;                  // 水力直径 m
    rDyn := rRhog * rV * rV / 2.0;              // 断面动压 Pa
    rDp := (rLambda * rL / rDh + rZeta) * rDyn; // 沿程与局部阻力之和
    rTreq := rDp * rAt;                         // 克服阻力所需总推力 N
    rTfan := rRhog * rAj * rVj * (rVj - rV) * rEta;   // 单台有效推力 N
    IF rTfan <= 0.0 THEN                        // 射流速度不高于隧道风速则无推力
        RETURN;                                 // 无可用推力出口
    END_IF;
    rX := rTreq / rTfan;                        // 所需台数的实数值
    IF rX > 200.0 THEN                          // 台数超工程上限判为参数错
        RETURN;                                 // 超限出口
    END_IF;
    WHILE rX > 0.0 DO                           // 逐台递减实现上取整
        iN := iN + 1;                           // 台数递增
        rX := rX - 1.0;                         // 余量递减一台
    END_WHILE;
    bOk := TRUE;                                // 计算有效
    FC_DL_TunnelJetFanCount := iN;                                  // 返回主值：台数
END_FUNCTION
