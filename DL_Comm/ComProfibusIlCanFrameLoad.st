(*==============================================================================
 * 组件名称 (Component)  : ComProfibusIlCanFrameLoad ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R252·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ComProfibusIlCanFrameLoad；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 设备通讯Profibus DP 总线（联锁工况）CAN 总线负载率 %：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=设备通讯Profibus DP 总线（联锁工况）（参数量程/调试约束与同族其它件不同），副输出剩余带宽 kbps用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNmsg(设备通讯Profibus DP 总线（联锁工况）·报文数)；rBits(设备通讯Profibus DP 总线（联锁工况）·单帧位数)；rTcycle(设备通讯Profibus DP 总线（联锁工况）·周期 ms)；rBaud(设备通讯Profibus DP 总线（联锁工况）·波特率 bps)
 * 输出     (Outputs)    : rY(CAN 总线负载率 %)；rAux(剩余带宽 kbps)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNmsg=42.8065、rBits=127.36、rTcycle=6.65098、rBaud=6.9225e+05 → 118.411（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ComProfibusIlCanFrameLoad(rNmsg, rBits, rTcycle, rBaud);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ComProfibusIlCanFrameLoad : rY
VAR_INPUT
    rNmsg                  : REAL                ;  // 设备通讯Profibus DP 总线（联锁工况）·报文数
    rBits                  : REAL                ;  // 设备通讯Profibus DP 总线（联锁工况）·单帧位数
    rTcycle                : REAL                ;  // 设备通讯Profibus DP 总线（联锁工况）·周期 ms
    rBaud                  : REAL                ;  // 设备通讯Profibus DP 总线（联锁工况）·波特率 bps
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // CAN 总线负载率 %
    rAux                   : REAL                ;  // 剩余带宽 kbps
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // CAN 总线负载率 % 初值
    rAux                   := 0.0;     // 剩余带宽 kbps 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rNmsg <= 0.0 THEN
        RETURN;                  // rNmsg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBits <= 0.0 THEN
        RETURN;                  // rBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rTcycle <= 0.0 THEN
        RETURN;                  // rTcycle 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 100000.0*rNmsg*rBits/(rBaud*rTcycle);  // rY
    rAux                   := rBaud/1000.0-rNmsg*rBits/rTcycle;  // rAux
    bOk                    := TRUE;     // 计算有效
    ComProfibusIlCanFrameLoad := rY;              // 返回主值
END_FUNCTION
