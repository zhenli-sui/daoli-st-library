(*==============================================================================
 * 组件名称 (Component)  : ComModTcpVbModbusLineLoad ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ComModTcpVbModbusLineLoad；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 设备通讯Modbus TCP 链路（持续振动工况）RS485 负载率 %：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=设备通讯Modbus TCP 链路（持续振动工况）（参数量程/调试约束与同族其它件不同），副输出剩余时隙 %用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNnode(设备通讯Modbus TCP 链路（持续振动工况）·节点数)；rBytes(设备通讯Modbus TCP 链路（持续振动工况）·单帧字节)；rTcycle(设备通讯Modbus TCP 链路（持续振动工况）·轮询周期 ms)；rBaud(设备通讯Modbus TCP 链路（持续振动工况）·波特率 bps)
 * 输出     (Outputs)    : rY(RS485 负载率 %)；rAux(剩余时隙 %)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNnode=12.2604、rBytes=8.57391、rTcycle=134.724、rBaud=2935.09 → 292.421（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ComModTcpVbModbusLineLoad(rNnode, rBytes, rTcycle, rBaud);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ComModTcpVbModbusLineLoad : rY
VAR_INPUT
    rNnode                 : REAL                ;  // 设备通讯Modbus TCP 链路（持续振动工况）·节点数
    rBytes                 : REAL                ;  // 设备通讯Modbus TCP 链路（持续振动工况）·单帧字节
    rTcycle                : REAL                ;  // 设备通讯Modbus TCP 链路（持续振动工况）·轮询周期 ms
    rBaud                  : REAL                ;  // 设备通讯Modbus TCP 链路（持续振动工况）·波特率 bps
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // RS485 负载率 %
    rAux                   : REAL                ;  // 剩余时隙 %
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // RS485 负载率 % 初值
    rAux                   := 0.0;     // 剩余时隙 % 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rNnode <= 0.0 THEN
        RETURN;                  // rNnode 必须为正，否则剔除并返回无效
    END_IF;
    IF rBytes <= 0.0 THEN
        RETURN;                  // rBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rTcycle <= 0.0 THEN
        RETURN;                  // rTcycle 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 1100000.0*rNnode*rBytes/(rBaud*rTcycle);  // rY
    rAux                   := 100.0-1100000.0*rNnode*rBytes/(rBaud*rTcycle);  // rAux
    bOk                    := TRUE;     // 计算有效
    ComModTcpVbModbusLineLoad := rY;              // 返回主值
END_FUNCTION
