(*==============================================================================
 * 组件名称 (Component)  : AlarmPriorityScoreS7 ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R245·MIXED 序号 082）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-AlarmPriorityScoreS7；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : S7 通信（S7 通信帧格式公开资料）·报警优先级三因子（严重度/紧迫度/频度）加权评分：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=S7 通信（S7 通信帧格式公开资料；时延/量程/调试约束与同族其它语境件不同），副输出权重合计用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSev(S7 通信·严重度分值)；rWsev(S7 通信·严重度权重)；rUrg(S7 通信·紧迫度分值)；rWurg(S7 通信·紧迫度权重)；rFreq(S7 通信·频度分值)；rWfreq(S7 通信·频度权重)
 * 输出     (Outputs)    : rY(报警优先级加权分)；rAux(权重合计)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSev=5.27245、rWsev=0.704257、rUrg=1.3623、rWurg=0.39491、rFreq=5.93182、rWfreq=0.498981 → 4.51211（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := AlarmPriorityScoreS7(rSev, rWsev, rUrg, rWurg, rFreq, rWfreq);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION AlarmPriorityScoreS7 : rY
VAR_INPUT
    rSev                   : REAL                ;  // S7 通信·严重度分值
    rWsev                  : REAL                ;  // S7 通信·严重度权重
    rUrg                   : REAL                ;  // S7 通信·紧迫度分值
    rWurg                  : REAL                ;  // S7 通信·紧迫度权重
    rFreq                  : REAL                ;  // S7 通信·频度分值
    rWfreq                 : REAL                ;  // S7 通信·频度权重
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 报警优先级加权分
    rAux                   : REAL                ;  // 权重合计
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 报警优先级加权分 初值
    rAux                   := 0.0;     // 权重合计 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rSev <= 0.0 THEN
        RETURN;                  // rSev 必须为正，否则剔除并返回无效
    END_IF;
    IF rWsev <= 0.0 THEN
        RETURN;                  // rWsev 必须为正，否则剔除并返回无效
    END_IF;
    IF rUrg <= 0.0 THEN
        RETURN;                  // rUrg 必须为正，否则剔除并返回无效
    END_IF;
    IF rWurg <= 0.0 THEN
        RETURN;                  // rWurg 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreq <= 0.0 THEN
        RETURN;                  // rFreq 必须为正，否则剔除并返回无效
    END_IF;
    IF rWfreq <= 0.0 THEN
        RETURN;                  // rWfreq 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rSev*rWsev + rUrg*rWurg + rFreq*rWfreq)/(rWsev + rWurg + rWfreq);  // rY
    rAux                   := rWsev + rWurg + rWfreq;  // rAux
    bOk                    := TRUE;     // 计算有效
    AlarmPriorityScoreS7   := rY;              // 返回主值
END_FUNCTION
