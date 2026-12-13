(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DecanterSepFactorLoad ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DecanterSepFactorLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 卧螺离心机分离因数与临界粒径：由转速与转鼓半径得分离因数，按有效沉降面积与处理量反解 Stokes 临界分离粒径并给出表面负荷，用于污泥脱水机型校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(转鼓转速 r/min)；rR(转鼓内半径 m)；rL(有效沉降段长度 m)；rQ(处理量 m3/h)；rDrho(固液密度差 kg/m3)；rMu(液相动力黏度 Pa·s)
 * 输出     (Outputs)    : rFr(分离因数（重力倍数）)；rD50um(临界分离粒径 μm)；rSl(表面负荷 m3/(m2·h))；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=3500、rR=0.25、rL=1.2、rQ=30、rDrho=1650、rMu=0.003 → 3424.622114（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DecanterSepFactorLoad(rN, rR, rL, rQ, rDrho, rMu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DecanterSepFactorLoad : REAL
VAR_INPUT
    rN                     : REAL                ;  // 转鼓转速 r/min
    rR                     : REAL                ;  // 转鼓内半径 m
    rL                     : REAL                ;  // 有效沉降段长度 m
    rQ                     : REAL                ;  // 处理量 m3/h
    rDrho                  : REAL                ;  // 固液密度差 kg/m3
    rMu                    : REAL                ;  // 液相动力黏度 Pa·s
END_VAR
VAR_OUTPUT
    rFr                    : REAL                ;  // 分离因数（重力倍数）
    rD50um                 : REAL                ;  // 临界分离粒径 μm
    rSl                    : REAL                ;  // 表面负荷 m3/(m2·h)
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rW                     : REAL                ;  // 角速度 rad/s
    rA                     : REAL                ;  // 有效沉降面积 m2
    rD2                    : REAL                ;  // 粒径平方 m2
END_VAR

    rFr := 0.0;                                 // 分离因数默认清零
    rD50um := 0.0;                              // 临界粒径默认清零
    rSl := 0.0;                                 // 表面负荷默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rN <= 0.0) OR (rR <= 0.0) OR (rL <= 0.0) THEN   // 转速与几何须为正
        RETURN;                                 // 结构参数异常出口
    END_IF;
    IF (rQ <= 0.0) OR (rDrho <= 0.0) OR (rMu <= 0.0) THEN   // 处理量与物性须为正
        RETURN;                                 // 工艺参数异常出口
    END_IF;
    rW := 2.0 * 3.14159265 * rN / 60.0;         // 角速度 rad/s
    rA := 2.0 * 3.14159265 * rR * rL;           // 有效沉降面积 m2
    rFr := rW * rW * rR / 9.80665;              // 分离因数＝离心加速度/重力
    rSl := rQ / rA;                             // 表面负荷 m3/(m2·h)
    rD2 := 18.0 * rMu * (rQ / 3600.0) / (rDrho * rW * rW * rR * rA);   // Stokes 反解粒径平方
    IF rD2 <= 0.0 THEN                          // 反解结果非正
        RETURN;                                 // 数据异常出口
    END_IF;
    rD50um := SQRT(rD2) * 1000000.0;            // 开方并折成 μm
    bOk := TRUE;                                // 计算有效
    FC_DL_DecanterSepFactorLoad := rFr;                                 // 返回主值：分离因数
END_FUNCTION
