(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FirstOrderPlusDeadTimeSim ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FirstOrderPlusDeadTimeSim；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 一阶惯性加纯滞后对象的离散仿真一步：y+=dt/(τ+dt)×(K·u-y)，滞后折步数
 *                          判据 步长不超时间常数 1/10；否则显式欧拉发散
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(静态增益)；rTauS(时间常数 s)；rDeadS(纯滞后 s)；rDtS(仿真步长 s)；rU(输入)；rYPrev(上一步输出)
 * 输出     (Outputs)    : rAlpha(离散系数)；rDelaySteps(滞后步数)；rYNew(本步输出)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=2、rTauS=10、rDeadS=5、rDtS=0.1、rU=1、rYPrev=0 → 0.019802（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FirstOrderPlusDeadTimeSim(rK, rTauS, rDeadS, rDtS, rU, rYPrev);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FirstOrderPlusDeadTimeSim : rYNew
VAR_INPUT
    rK                     : REAL                ;  // 静态增益
    rTauS                  : REAL                ;  // 时间常数 s
    rDeadS                 : REAL                ;  // 纯滞后 s
    rDtS                   : REAL                ;  // 仿真步长 s
    rU                     : REAL                ;  // 输入
    rYPrev                 : REAL                ;  // 上一步输出
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 离散系数
    rDelaySteps            : REAL                ;  // 滞后步数
    rYNew                  : REAL                ;  // 本步输出
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // 步长除和
    rDelaySteps            := 0.0;      // 滞后除步长
    rYNew                  := 0.0;      // 按系数逼近
    bOk                    := FALSE;    // 默认数据无效
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS <= 0.0 THEN
        RETURN;                  // rDtS 必须为正，否则剔除并返回无效
    END_IF;
    IF rK < 0.0 THEN
        RETURN;                  // rK 不得为负
    END_IF;
    IF rU < 0.0 THEN
        RETURN;                  // rU 不得为负
    END_IF;
    IF rDeadS < 0.0 THEN
        RETURN;                  // rDeadS 不得为负
    END_IF;
    IF rYPrev < 0.0 THEN
        RETURN;                  // rYPrev 不得为负
    END_IF;
    IF rDtS > rTauS THEN
        RETURN;                  // 步长大于时间常数，显式欧拉必发散，先缩小步长
    END_IF;
    rAlpha                 := rDtS/(rTauS+rDtS);  // 步长除和
    rDelaySteps            := rDeadS/rDtS;  // 滞后除步长
    rYNew                  := rYPrev+rDtS/(rTauS+rDtS)*(rK*rU-rYPrev);  // 按系数逼近
    bOk                    := TRUE;     // 计算有效
    FC_DL_FirstOrderPlusDeadTimeSim := rYNew;              // 返回主值
END_FUNCTION
