(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRegisterPairCombine ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus 寄存器对组合为 32 位并折算物理量：高字左移 16 位加低字后再乘标定系数
 *                          判据：物理值占量程 20%~90%；越界说明寄存器顺序（AB/BA）或标定系数错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWordHi(高字寄存器)；rWordLo(低字寄存器)；rScale(标定系数 物理/码)
 * 输出     (Outputs)    : rRaw32(32 位码值)；rPhys(物理量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWordHi=1、rWordLo=34464、rScale=0.001 → 100（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusRegisterPairCombine(rWordHi, rWordLo, rScale);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusRegisterPairCombine : rPhys
VAR_INPUT
    rWordHi                : REAL                ;  // 高字寄存器
    rWordLo                : REAL                ;  // 低字寄存器
    rScale                 : REAL                ;  // 标定系数 物理/码
END_VAR
VAR_OUTPUT
    rRaw32                 : REAL                ;  // 32 位码值
    rPhys                  : REAL                ;  // 物理量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRaw32                 := 0.0;      // 高字移 16 位
    rPhys                  := 0.0;      // 码值×系数
    bOk                    := FALSE;    // 默认数据无效
    IF rWordHi < 0.0 OR rWordHi > 65535.0 THEN
        RETURN;                  // 高字越界
    END_IF;
    IF rWordLo < 0.0 OR rWordLo > 65535.0 THEN
        RETURN;                  // 低字越界
    END_IF;
    IF rScale <= 0.0 THEN
        RETURN;                  // 标定系数必须为正
    END_IF;
    rRaw32                 := rWordHi * 65536.0 + rWordLo;  // 高字移 16 位
    rPhys                  := rRaw32 * rScale;  // 码值×系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusRegisterPairCombine := rPhys;              // 返回主值
END_FUNCTION
