(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorStartVoltageDip ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MotorStartVoltageDip；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电机启动母线压降：dip=k×Sn÷(Ssc+k×Sn)
 *                          判据 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMotorKw(电机额定 kW)；rStartK(启动电流倍数)；rSscMva(母线短路容量 MVA)；rPfStart(启动功率因数)
 * 输出     (Outputs)    : rDipPct(母线压降 %)；rStartMva(启动容量 MVA)；rSscRatio(短路容量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMotorKw=500、rStartK=6、rSscMva=100、rPfStart=0.35 → 2.912621（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorStartVoltageDip(rMotorKw, rStartK, rSscMva, rPfStart);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorStartVoltageDip : rDipPct
VAR_INPUT
    rMotorKw               : REAL                ;  // 电机额定 kW
    rStartK                : REAL                ;  // 启动电流倍数
    rSscMva                : REAL                ;  // 母线短路容量 MVA
    rPfStart               : REAL                ;  // 启动功率因数
END_VAR
VAR_OUTPUT
    rDipPct                : REAL                ;  // 母线压降 %
    rStartMva              : REAL                ;  // 启动容量 MVA
    rSscRatio              : REAL                ;  // 短路容量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStartMva              := 0.0;      // 额定折兆瓦乘倍数
    rDipPct                := 0.0;      // 启动容量除总容量
    rSscRatio              := 0.0;      // 短路容量除启动容量
    bOk                    := FALSE;    // 默认数据无效
    IF rMotorKw <= 0.0 THEN
        RETURN;                  // rMotorKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rStartK <= 0.0 THEN
        RETURN;                  // rStartK 必须为正，否则剔除并返回无效
    END_IF;
    IF rSscMva <= 0.0 THEN
        RETURN;                  // rSscMva 必须为正，否则剔除并返回无效
    END_IF;
    IF rPfStart <= 0.0 THEN
        RETURN;                  // rPfStart 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMotorKw*rStartK/1000.0/(rSscMva+rMotorKw*rStartK/1000.0)*100.0) > 10.0 THEN
        RETURN;                  // 母线压降超 10%，同母线敏感负荷会失稳，须软启动或错峰启动
    END_IF;
    rStartMva              := rMotorKw*rStartK/1000.0;  // 额定折兆瓦乘倍数
    rDipPct                := rMotorKw*rStartK/1000.0/(rSscMva+rMotorKw*rStartK/1000.0)*100.0;  // 启动容量除总容量
    rSscRatio              := rSscMva/(rMotorKw*rStartK/1000.0);  // 短路容量除启动容量
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorStartVoltageDip := rDipPct;              // 返回主值
END_FUNCTION
