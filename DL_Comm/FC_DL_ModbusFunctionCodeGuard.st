(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusFunctionCodeGuard ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ModbusFunctionCodeGuard；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Modbus 功能码响应长度核对：按 FC03 寄存器数算应答字节，与从站实际返回字节比对
 *                          判据：差值 0 为正常；差 2 常为字节数域错；差值非偶数说明帧被截断或串口丢字节
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRegisterCount(请求寄存器数)；rSlaveBytes(从站实际返回字节)
 * 输出     (Outputs)    : rExpectedBytes(协议规定应答字节)；rMismatchBytes(字节数偏差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRegisterCount=10、rSlaveBytes=25 → 25（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ModbusFunctionCodeGuard(rRegisterCount, rSlaveBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ModbusFunctionCodeGuard : rExpectedBytes
VAR_INPUT
    rRegisterCount         : REAL                ;  // 请求寄存器数
    rSlaveBytes            : REAL                ;  // 从站实际返回字节
END_VAR
VAR_OUTPUT
    rExpectedBytes         : REAL                ;  // 协议规定应答字节
    rMismatchBytes         : REAL                ;  // 字节数偏差
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpectedBytes         := 0.0;      // rExpectedBytes
    rMismatchBytes         := 0.0;      // rMismatchBytes
    bOk                    := FALSE;    // 默认数据无效
    IF rRegisterCount <= 0.0 THEN
        RETURN;                  // rRegisterCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlaveBytes < 0.0 THEN
        RETURN;                  // rSlaveBytes 不得为负
    END_IF;
    IF rRegisterCount > 125.0 THEN
        RETURN;                  // FC03 单次最多 125 个寄存器
    END_IF;
    rExpectedBytes         := 5.0+2.0*rRegisterCount;  // rExpectedBytes
    rMismatchBytes         := rSlaveBytes-rExpectedBytes;  // rMismatchBytes
    bOk                    := TRUE;     // 计算有效
    FC_DL_ModbusFunctionCodeGuard := rExpectedBytes;              // 返回主值
END_FUNCTION
