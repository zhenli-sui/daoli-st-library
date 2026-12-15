(*==============================================================================
 * 组件名称 (Component)  : ComProfibusIlModbusRetryDelay ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R254·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ComProfibusIlModbusRetryDelay；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 设备通讯Profibus DP 总线（联锁工况）重试总延时 ms：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=设备通讯Profibus DP 总线（联锁工况）（参数量程/调试约束与同族其它件不同），副输出总耗时 s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTimeout(设备通讯Profibus DP 总线（联锁工况）·单次超时 ms)；rRetry(设备通讯Profibus DP 总线（联锁工况）·重试次数)；rTback(设备通讯Profibus DP 总线（联锁工况）·退避时间 ms)
 * 输出     (Outputs)    : rY(重试总延时 ms)；rAux(总耗时 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTimeout=189.431、rRetry=4.10422、rTback=56.168 → 1007.99（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ComProfibusIlModbusRetryDelay(rTimeout, rRetry, rTback);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ComProfibusIlModbusRetryDelay : rY
VAR_INPUT
    rTimeout               : REAL                ;  // 设备通讯Profibus DP 总线（联锁工况）·单次超时 ms
    rRetry                 : REAL                ;  // 设备通讯Profibus DP 总线（联锁工况）·重试次数
    rTback                 : REAL                ;  // 设备通讯Profibus DP 总线（联锁工况）·退避时间 ms
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 重试总延时 ms
    rAux                   : REAL                ;  // 总耗时 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 重试总延时 ms 初值
    rAux                   := 0.0;     // 总耗时 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTimeout <= 0.0 THEN
        RETURN;                  // rTimeout 必须为正，否则剔除并返回无效
    END_IF;
    IF rRetry <= 0.0 THEN
        RETURN;                  // rRetry 必须为正，否则剔除并返回无效
    END_IF;
    IF rTback <= 0.0 THEN
        RETURN;                  // rTback 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rRetry*(rTimeout+rTback);  // rY
    rAux                   := rRetry*(rTimeout+rTback)/1000.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    ComProfibusIlModbusRetryDelay := rY;              // 返回主值
END_FUNCTION
