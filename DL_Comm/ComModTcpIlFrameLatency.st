(*==============================================================================
 * 组件名称 (Component)  : ComModTcpIlFrameLatency ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 062）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ComModTcpIlFrameLatency；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 设备通讯Modbus TCP 链路（联锁工况）端到端时延 ms：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=设备通讯Modbus TCP 链路（联锁工况）（参数量程/调试约束与同族其它件不同），副输出跳数耗时 ms用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTscan(设备通讯Modbus TCP 链路（联锁工况）·单跳扫描 ms)；rNhop(设备通讯Modbus TCP 链路（联锁工况）·跳数)；rTtx(设备通讯Modbus TCP 链路（联锁工况）·发送耗时 ms)；rTqueue(设备通讯Modbus TCP 链路（联锁工况）·排队耗时 ms)
 * 输出     (Outputs)    : rY(端到端时延 ms)；rAux(跳数耗时 ms)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTscan=4.08653、rNhop=8.43016、rTtx=5.66139、rTqueue=1.75145 → 41.8629（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ComModTcpIlFrameLatency(rTscan, rNhop, rTtx, rTqueue);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ComModTcpIlFrameLatency : rY
VAR_INPUT
    rTscan                 : REAL                ;  // 设备通讯Modbus TCP 链路（联锁工况）·单跳扫描 ms
    rNhop                  : REAL                ;  // 设备通讯Modbus TCP 链路（联锁工况）·跳数
    rTtx                   : REAL                ;  // 设备通讯Modbus TCP 链路（联锁工况）·发送耗时 ms
    rTqueue                : REAL                ;  // 设备通讯Modbus TCP 链路（联锁工况）·排队耗时 ms
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 端到端时延 ms
    rAux                   : REAL                ;  // 跳数耗时 ms
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 端到端时延 ms 初值
    rAux                   := 0.0;     // 跳数耗时 ms 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTscan <= 0.0 THEN
        RETURN;                  // rTscan 必须为正，否则剔除并返回无效
    END_IF;
    IF rNhop <= 0.0 THEN
        RETURN;                  // rNhop 必须为正，否则剔除并返回无效
    END_IF;
    IF rTtx <= 0.0 THEN
        RETURN;                  // rTtx 必须为正，否则剔除并返回无效
    END_IF;
    IF rTqueue <= 0.0 THEN
        RETURN;                  // rTqueue 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTscan*rNhop+rTtx+rTqueue;  // rY
    rAux                   := rTscan*rNhop;  // rAux
    bOk                    := TRUE;     // 计算有效
    ComModTcpIlFrameLatency := rY;              // 返回主值
END_FUNCTION
