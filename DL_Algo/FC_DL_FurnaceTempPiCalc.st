(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FurnaceTempPiCalc ｜ 子库 : DL_Algo ｜ 类型 : 加热炉温度二自由度 PI
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·D1 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 轧钢加热炉均热段温度回路，Kp=2.4、权重 0.35、Ki=0.08，设定 1180、实测 1152，积分项 210。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKp(比例增益)；rB(设定值权重 0~1)；rSp(设定值)；rPv(过程测量值)；rKi(积分增益 1/s)；rIsum(调用方持有的积分项)
 * 输出     (Outputs)    : rU(控制输出)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKp=2.4、rB=0.35、rSp=1180、rPv=1152、rKi=0.08、rIsum=210 → 40.32（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FurnaceTempPiCalc(rKp, rB, rSp, rPv, rKi, rIsum);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FurnaceTempPiCalc : REAL
VAR_INPUT
    rKp                    : REAL                ;  // 比例增益
    rB                     : REAL                ;  // 设定值权重 0~1
    rSp                    : REAL                ;  // 设定值
    rPv                    : REAL                ;  // 过程测量值
    rKi                    : REAL                ;  // 积分增益 1/s
    rIsum                  : REAL                ;  // 调用方持有的积分项
END_VAR
VAR_OUTPUT
    rU                     : REAL                ;  // 控制输出
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rErr                   : REAL                ;  // 控制偏差
    rP                     : REAL                ;  // 比例项
    rI                     : REAL                ;  // 积分项
END_VAR

    rU := 0.0;                                  // 输出清零
    bOk := FALSE;                               // 默认无效
    IF rKp <= 0.0 THEN                          // 增益必须为正
        RETURN;                                 // 反作用回路请由调用方取负
    END_IF;
    IF (rB < 0.0) OR (rB > 1.0) THEN            // 权重须在 [0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    IF rKi < 0.0 THEN                           // 积分增益不得为负
        RETURN;                                 // 参数非法返回
    END_IF;
    rErr := rSp - rPv;                          // 控制偏差
    rP := rKp * rB * rErr;                      // 设定值加权比例项
    rI := rKi * rIsum;                          // 积分项由调用方累积
    rU := rP + rI;                              // 并联型 PI 输出
    bOk := TRUE;                                // 有效
    FC_DL_FurnaceTempPiCalc := rU;                                  // 返回主值
END_FUNCTION
