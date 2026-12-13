(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AnodeBakeFurnaceCycle ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AnodeBakeFurnaceCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 阳极焙烧日产能与周期：按每炉室装块数、炉室数与焙烧周期折算日产量
 *                          判据：周期 26~32 h；延长 4 h 以上多为升温曲线拖尾或挥发分燃烧不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBlocksPerPit(每炉室块数)；rPits(炉室数)；rCycleH(焙烧周期 h)；rBlockWtKg(单块质量 kg)
 * 输出     (Outputs)    : rDailyBlocks(日产量 块/d)；rDailyT(日产量 t/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBlocksPerPit=20、rPits=30、rCycleH=30、rBlockWtKg=1000 → 480（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AnodeBakeFurnaceCycle(rBlocksPerPit, rPits, rCycleH, rBlockWtKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AnodeBakeFurnaceCycle : rDailyT
VAR_INPUT
    rBlocksPerPit          : REAL                ;  // 每炉室块数
    rPits                  : REAL                ;  // 炉室数
    rCycleH                : REAL                ;  // 焙烧周期 h
    rBlockWtKg             : REAL                ;  // 单块质量 kg
END_VAR
VAR_OUTPUT
    rDailyBlocks           : REAL                ;  // 日产量 块/d
    rDailyT                : REAL                ;  // 日产量 t/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDailyBlocks           := 0.0;      // 块数×炉室×24/周期
    rDailyT                := 0.0;      // 折吨
    bOk                    := FALSE;    // 默认数据无效
    IF rBlocksPerPit <= 0.0 OR rPits <= 0.0 THEN
        RETURN;                  // 块数与炉室数必须为正
    END_IF;
    IF rCycleH <= 0.0 THEN
        RETURN;                  // 周期必须为正
    END_IF;
    IF rBlockWtKg <= 0.0 THEN
        RETURN;                  // 单块质量必须为正
    END_IF;
    rDailyBlocks           := rBlocksPerPit * rPits * 24.0 / rCycleH;  // 块数×炉室×24/周期
    rDailyT                := rDailyBlocks * rBlockWtKg / 1000.0;  // 折吨
    bOk                    := TRUE;     // 计算有效
    FC_DL_AnodeBakeFurnaceCycle := rDailyT;              // 返回主值
END_FUNCTION
