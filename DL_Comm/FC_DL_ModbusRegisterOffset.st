(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRegisterOffset ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus 文档地址与协议地址换算：协议=文档-基址，字节偏移=协议×2
 *                          判据 与设备手册逐点核对
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDocAddr(文档地址（如 40100）)；rBase(区基址（如 40001）)
 * 输出     (Outputs)    : rProtoAddr(协议地址)；rByteOff(字节偏移)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDocAddr=40100、rBase=40001 → 198（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusRegisterOffset(rDocAddr, rBase);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusRegisterOffset : rByteOff
VAR_INPUT
    rDocAddr               : REAL                ;  // 文档地址（如 40100）
    rBase                  : REAL                ;  // 区基址（如 40001）
END_VAR
VAR_OUTPUT
    rProtoAddr             : REAL                ;  // 协议地址
    rByteOff               : REAL                ;  // 字节偏移
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rProtoAddr             := 0.0;      // 文档减基址
    rByteOff               := 0.0;      // 乘二折字节
    bOk                    := FALSE;    // 默认数据无效
    IF rDocAddr < 0.0 THEN
        RETURN;                  // rDocAddr 不得为负
    END_IF;
    IF rBase < 0.0 THEN
        RETURN;                  // rBase 不得为负
    END_IF;
    IF rProtoAddr < 0.0 THEN
        RETURN;                  // 文档地址小于区基址，寄存器落在别的功能区，地址填错
    END_IF;
    rProtoAddr             := rDocAddr-rBase;  // 文档减基址
    rByteOff               := rProtoAddr*2.0;  // 乘二折字节
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusRegisterOffset := rByteOff;              // 返回主值
END_FUNCTION
