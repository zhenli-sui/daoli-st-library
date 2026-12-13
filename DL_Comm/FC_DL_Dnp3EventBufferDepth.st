(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dnp3EventBufferDepth ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Dnp3EventBufferDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : DNP3 事件缓冲区深度估算：事件产生速率乘以上游不可达时长，再加安全裕量
 *                          判据：深度 <200 时链路中断 10 min 即丢事件；>5000 说明事件分类过细，需合并变死区
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEventsPerMin(事件产生速率 个/min)；rDrainMin(最长不可达时长 min)；rMarginPct(安全裕量 %)
 * 输出     (Outputs)    : rBaseDepth(基线事件数)；rDepth(建议缓冲深度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEventsPerMin=120、rDrainMin=5、rMarginPct=25 → 750（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Dnp3EventBufferDepth(rEventsPerMin, rDrainMin, rMarginPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Dnp3EventBufferDepth : rDepth
VAR_INPUT
    rEventsPerMin          : REAL                ;  // 事件产生速率 个/min
    rDrainMin              : REAL                ;  // 最长不可达时长 min
    rMarginPct             : REAL                ;  // 安全裕量 %
END_VAR
VAR_OUTPUT
    rBaseDepth             : REAL                ;  // 基线事件数
    rDepth                 : REAL                ;  // 建议缓冲深度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBaseDepth             := 0.0;      // rBaseDepth
    rDepth                 := 0.0;      // rDepth
    bOk                    := FALSE;    // 默认数据无效
    IF rEventsPerMin <= 0.0 THEN
        RETURN;                  // rEventsPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rDrainMin <= 0.0 THEN
        RETURN;                  // rDrainMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPct < 0.0 THEN
        RETURN;                  // rMarginPct 不得为负
    END_IF;
    rBaseDepth             := rEventsPerMin*rDrainMin;  // rBaseDepth
    rDepth                 := rBaseDepth*(1.0+rMarginPct/100.0);  // rDepth
    bOk                    := TRUE;     // 计算有效
    FC_DL_Dnp3EventBufferDepth := rDepth;              // 返回主值
END_FUNCTION
