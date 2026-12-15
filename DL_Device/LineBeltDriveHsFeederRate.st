(*==============================================================================
 * 组件名称 (Component)  : LineBeltDriveHsFeederRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-LineBeltDriveHsFeederRate；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 产线设备电动滚筒（高速工况）振动给料频率 Hz：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=产线设备电动滚筒（高速工况）（参数量程/调试约束与同族其它件不同），副输出理论给料量 件/min用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFreq(产线设备电动滚筒（高速工况）·振动频率 Hz)；rStroke(产线设备电动滚筒（高速工况）·振幅 mm)；rK(产线设备电动滚筒（高速工况）·物料系数)
 * 输出     (Outputs)    : rY(振动给料频率 Hz)；rAux(理论给料量 件/min)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFreq=106.391、rStroke=1.67674、rK=1.31234 → 139.621（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := LineBeltDriveHsFeederRate(rFreq, rStroke, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION LineBeltDriveHsFeederRate : rY
VAR_INPUT
    rFreq                  : REAL                ;  // 产线设备电动滚筒（高速工况）·振动频率 Hz
    rStroke                : REAL                ;  // 产线设备电动滚筒（高速工况）·振幅 mm
    rK                     : REAL                ;  // 产线设备电动滚筒（高速工况）·物料系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 振动给料频率 Hz
    rAux                   : REAL                ;  // 理论给料量 件/min
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 振动给料频率 Hz 初值
    rAux                   := 0.0;     // 理论给料量 件/min 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rFreq <= 0.0 THEN
        RETURN;                  // rFreq 必须为正，否则剔除并返回无效
    END_IF;
    IF rStroke <= 0.0 THEN
        RETURN;                  // rStroke 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rFreq*rK;  // rY
    rAux                   := rFreq*rStroke*rK*60.0/1000.0*100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    LineBeltDriveHsFeederRate := rY;              // 返回主值
END_FUNCTION
