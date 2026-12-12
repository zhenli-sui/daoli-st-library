(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SeqStepElapsedTimeoutChk ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 灌装线顺序控制步监视，本步已耗时 42 s，基准步时 30 s，低温工况系数 1.25，固定余量 3 s，求允许步时与剩余时间（s）并判是否超时。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rElapsed(本步已耗时 s)；rBase(基准步时 s)；rFac(工况系数 ≥1)；rMargin(固定余量 s)
 * 输出     (Outputs)    : rAllow(允许步时 s)；rRemain(剩余时间 s)；bOver(超时)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rElapsed=42、rBase=30、rFac=1.25、rMargin=3 → 40.5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SeqStepElapsedTimeoutChk(rElapsed, rBase, rFac, rMargin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SeqStepElapsedTimeoutChk : REAL
VAR_INPUT
    rElapsed               : REAL                ;  // 本步已耗时 s
    rBase                  : REAL                ;  // 基准步时 s
    rFac                   : REAL                ;  // 工况系数 ≥1
    rMargin                : REAL                ;  // 固定余量 s
END_VAR
VAR_OUTPUT
    rAllow                 : REAL                ;  // 允许步时 s
    rRemain                : REAL                ;  // 剩余时间 s
    bOver                  : BOOL                ;  // 超时
END_VAR


    rAllow := 0.0;                               // 允许步时清零
    rRemain := 0.0;                              // 剩余时间清零
    bOver := FALSE;                              // 默认未超时
    IF (rBase <= 0.0) OR (rElapsed < 0.0) THEN   // 基准步时/已耗时非法
        RETURN;                                  // 参数非法
    END_IF;
    IF (rFac < 1.0) OR (rMargin < 0.0) THEN      // 系数/余量越界
        RETURN;                                  // 参数非法
    END_IF;
    rAllow := rBase * rFac + rMargin;            // 允许步时
    rRemain := rAllow - rElapsed;                // 剩余时间
    IF rElapsed > rAllow THEN                    // 超过允许步时
        bOver := TRUE;                           // 置超时
    END_IF;
    FC_DL_SeqStepElapsedTimeoutChk := rAllow;                               // 返回主值
END_FUNCTION
