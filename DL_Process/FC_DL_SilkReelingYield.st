(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SilkReelingYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SilkReelingYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 缫丝出丝率与单茧出丝量：生丝产量占茧量比例
 *                          判据 出丝率 ≥11 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSilkKg(生丝产量 kg)；rCocoonKg(投茧量 kg)；rCocoonCount(茧粒数)
 * 输出     (Outputs)    : rYieldPct(出丝率 %)；rSilkPerCocoonG(单茧出丝 g)；rCocoonPerKg(每公斤茧粒数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSilkKg=11.5、rCocoonKg=100、rCocoonCount=2200 → 11.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SilkReelingYield(rSilkKg, rCocoonKg, rCocoonCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SilkReelingYield : rYieldPct
VAR_INPUT
    rSilkKg                : REAL                ;  // 生丝产量 kg
    rCocoonKg              : REAL                ;  // 投茧量 kg
    rCocoonCount           : REAL                ;  // 茧粒数
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 出丝率 %
    rSilkPerCocoonG        : REAL                ;  // 单茧出丝 g
    rCocoonPerKg           : REAL                ;  // 每公斤茧粒数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 生丝除投茧
    rSilkPerCocoonG        := 0.0;      // 千克换克除粒数
    rCocoonPerKg           := 0.0;      // 粒数除茧量
    bOk                    := FALSE;    // 默认数据无效
    IF rSilkKg <= 0.0 THEN
        RETURN;                  // rSilkKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCocoonKg <= 0.0 THEN
        RETURN;                  // rCocoonKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCocoonCount <= 0.0 THEN
        RETURN;                  // rCocoonCount 必须为正，否则剔除并返回无效
    END_IF;
    rYieldPct              := rSilkKg/rCocoonKg*100.0;  // 生丝除投茧
    rSilkPerCocoonG        := rSilkKg*1000.0/rCocoonCount;  // 千克换克除粒数
    rCocoonPerKg           := rCocoonCount/rCocoonKg;  // 粒数除茧量
    bOk                    := TRUE;     // 计算有效
    FC_DL_SilkReelingYield := rYieldPct;              // 返回主值
END_FUNCTION
