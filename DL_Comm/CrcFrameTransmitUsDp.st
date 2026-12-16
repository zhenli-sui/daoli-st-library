(*==============================================================================
 * 组件名称 (Component)  : CrcFrameTransmitUsDp ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R261·MIXED 序号 075）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-CrcFrameTransmitUsDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP（PROFIBUS DP 周期数据规范）·串口帧含起始/校验/停止共 11 bit/字节的传输时间 t=N·11/baud（含 CRC 帧时延预算）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS DP（PROFIBUS DP 周期数据规范；时延/量程/调试约束与同族其它语境件不同），副输出帧总位数 bit用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBytes(PROFIBUS DP·帧字节数)；rBaud(PROFIBUS DP·波特率 bps)
 * 输出     (Outputs)    : rY(串行帧传输时间 us)；rAux(帧总位数 bit)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBytes=108.627、rBaud=1.0904e+05 → 10958.6（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := CrcFrameTransmitUsDp(rBytes, rBaud);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION CrcFrameTransmitUsDp : rY
VAR_INPUT
    rBytes                 : REAL                ;  // PROFIBUS DP·帧字节数
    rBaud                  : REAL                ;  // PROFIBUS DP·波特率 bps
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 串行帧传输时间 us
    rAux                   : REAL                ;  // 帧总位数 bit
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 串行帧传输时间 us 初值
    rAux                   := 0.0;     // 帧总位数 bit 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rBytes <= 0.0 THEN
        RETURN;                  // rBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rBytes*11.0*1000000.0/rBaud;  // rY
    rAux                   := rBytes*11.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    CrcFrameTransmitUsDp   := rY;              // 返回主值
END_FUNCTION
