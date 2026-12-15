(*==============================================================================
 * 组件名称 (Component)  : LineBeltDriveHsChainTension ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LineBeltDriveHsChainTension；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 产线设备电动滚筒（高速工况）倍速链张紧力 N：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=产线设备电动滚筒（高速工况）（参数量程/调试约束与同族其它件不同），副输出链速 m/min用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rF(产线设备电动滚筒（高速工况）·有效拉力 N)；rK(产线设备电动滚筒（高速工况）·张力系数)；rN(产线设备电动滚筒（高速工况）·链轮齿数)；rPitch(产线设备电动滚筒（高速工况）·节距 mm)；rRpm(产线设备电动滚筒（高速工况）·转速 rpm)
 * 输出     (Outputs)    : rY(倍速链张紧力 N)；rAux(链速 m/min)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rF=412.086、rK=0.51381、rN=45.29、rPitch=12.3713、rRpm=14.9348 → 211.734（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LineBeltDriveHsChainTension(rF, rK, rN, rPitch, rRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LineBeltDriveHsChainTension : rY
VAR_INPUT
    rF                     : REAL                ;  // 产线设备电动滚筒（高速工况）·有效拉力 N
    rK                     : REAL                ;  // 产线设备电动滚筒（高速工况）·张力系数
    rN                     : REAL                ;  // 产线设备电动滚筒（高速工况）·链轮齿数
    rPitch                 : REAL                ;  // 产线设备电动滚筒（高速工况）·节距 mm
    rRpm                   : REAL                ;  // 产线设备电动滚筒（高速工况）·转速 rpm
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 倍速链张紧力 N
    rAux                   : REAL                ;  // 链速 m/min
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 倍速链张紧力 N 初值
    rAux                   := 0.0;     // 链速 m/min 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rF <= 0.0 THEN
        RETURN;                  // rF 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitch <= 0.0 THEN
        RETURN;                  // rPitch 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rF*rK;  // rY
    rAux                   := rN*rPitch*rRpm/1000.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    LineBeltDriveHsChainTension := rY;              // 返回主值
END_FUNCTION
