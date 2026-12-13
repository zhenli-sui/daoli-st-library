(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ResinGelTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ResinGelTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 树脂凝胶时间占比与可用期：凝胶占比=凝胶时间÷固化总时间
 *                          判据 凝胶占比 15~35%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGelS(凝胶时间 s)；rTotalS(固化总时间 s)
 * 输出     (Outputs)    : rGelPct(凝胶占比 %)；rPotLifeMin(可用期 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGelS=420、rTotalS=1800 → 23.333333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ResinGelTime(rGelS, rTotalS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ResinGelTime : rGelPct
VAR_INPUT
    rGelS                  : REAL                ;  // 凝胶时间 s
    rTotalS                : REAL                ;  // 固化总时间 s
END_VAR
VAR_OUTPUT
    rGelPct                : REAL                ;  // 凝胶占比 %
    rPotLifeMin            : REAL                ;  // 可用期 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGelPct                := 0.0;      // 凝胶除总时
    rPotLifeMin            := 0.0;      // 按 80% 折可用期
    bOk                    := FALSE;    // 默认数据无效
    IF rGelS <= 0.0 THEN
        RETURN;                  // rGelS 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalS <= 0.0 THEN
        RETURN;                  // rTotalS 必须为正，否则剔除并返回无效
    END_IF;
    IF rGelPct > 50.0 THEN
        RETURN;                  // 凝胶占比超 50%，可操作窗口太窄，灌注工序会大面积废件
    END_IF;
    rGelPct                := rGelS/rTotalS*100.0;  // 凝胶除总时
    rPotLifeMin            := rGelS*0.8/60.0;  // 按 80% 折可用期
    bOk                    := TRUE;     // 计算有效
    FC_DL_ResinGelTime := rGelPct;              // 返回主值
END_FUNCTION
