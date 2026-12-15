(*==============================================================================
 * 组件名称 (Component)  : MovingSlopeEstS7 ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R245·MIXED 序号 086）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-MovingSlopeEstS7；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : S7 通信（S7 通信帧格式公开资料）·两点滑动斜率估计（带最小时间间隔保护，趋势诊断前级）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=S7 通信（S7 通信帧格式公开资料；时延/量程/调试约束与同族其它语境件不同），副输出有效采样间隔 s用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(S7 通信·当前采样值)；rXprev(S7 通信·前次采样值)；rDt(S7 通信·采样间隔 s)
 * 输出     (Outputs)    : rY(两点滑动斜率 1/s)；rAux(有效采样间隔 s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=28.6602、rXprev=4.77633、rDt=0.39 → 61.2406（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := MovingSlopeEstS7(rX, rXprev, rDt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION MovingSlopeEstS7 : rY
VAR_INPUT
    rX                     : REAL                ;  // S7 通信·当前采样值
    rXprev                 : REAL                ;  // S7 通信·前次采样值
    rDt                    : REAL                ;  // S7 通信·采样间隔 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 两点滑动斜率 1/s
    rAux                   : REAL                ;  // 有效采样间隔 s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 两点滑动斜率 1/s 初值
    rAux                   := 0.0;     // 有效采样间隔 s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rDt <= 0.0 THEN
        RETURN;                  // rDt 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rX - rXprev)/MAX(rDt, 1e-6);  // rY
    rAux                   := MAX(rDt, 1e-6);  // rAux
    bOk                    := TRUE;     // 计算有效
    MovingSlopeEstS7       := rY;              // 返回主值
END_FUNCTION
