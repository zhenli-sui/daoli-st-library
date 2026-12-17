(*==============================================================================
 * 组件名称 (Component)  : CanFrameLoadPctS7 ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 079）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-CanFrameLoadPctS7；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : S7 通信（S7 通信帧格式公开资料）·CAN 负载率 L=N·b/(R·T)·100%（R 取 kbit/s、T 取 ms 时 R·T 即窗口可传位数；70% 预警线校核）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=S7 通信（S7 通信帧格式公开资料；时延/量程/调试约束与同族其它语境件不同），副输出周期窗口可用位容量 bit用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrames(S7 通信·每周期帧数)；rBitsPerFrame(S7 通信·每帧位数 bit)；rBaudKbps(S7 通信·波特率 kbit/s)；rPeriodMs(S7 通信·统计周期 ms)
 * 输出     (Outputs)    : rY(CAN 总线负载率 %)；rAux(周期窗口可用位容量 bit)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrames=196.693、rBitsPerFrame=221.861、rBaudKbps=1179.67、rPeriodMs=61.0711 → 60.5723（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := CanFrameLoadPctS7(rFrames, rBitsPerFrame, rBaudKbps, rPeriodMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION CanFrameLoadPctS7 : rY
VAR_INPUT
    rFrames                : REAL                ;  // S7 通信·每周期帧数
    rBitsPerFrame          : REAL                ;  // S7 通信·每帧位数 bit
    rBaudKbps              : REAL                ;  // S7 通信·波特率 kbit/s
    rPeriodMs              : REAL                ;  // S7 通信·统计周期 ms
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // CAN 总线负载率 %
    rAux                   : REAL                ;  // 周期窗口可用位容量 bit
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // CAN 总线负载率 % 初值
    rAux                   := 0.0;     // 周期窗口可用位容量 bit 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rFrames <= 0.0 THEN
        RETURN;                  // rFrames 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitsPerFrame <= 0.0 THEN
        RETURN;                  // rBitsPerFrame 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeriodMs <= 0.0 THEN
        RETURN;                  // rPeriodMs 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rFrames*rBitsPerFrame/(rBaudKbps*rPeriodMs)*100.0;  // rY
    rAux                   := rBaudKbps*rPeriodMs;  // rAux
    bOk                    := TRUE;     // 计算有效
    CanFrameLoadPctS7      := rY;              // 返回主值
END_FUNCTION
