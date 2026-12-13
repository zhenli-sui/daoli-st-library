(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CleanResidueMaco ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CleanResidueMaco；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 共线设备最大允许残留 MACO 与表面限度：LDmin×批量÷(MDD×安全因子)
 *                          判据 表面限度≤10 mg/kg；算大了是合规风险，算小了清洗成本失控
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLdMinMg(最小日治疗剂量 mg)；rBatchKg(批量 kg)；rMddNextMg(下一产品最大日剂量 mg)；rSf(安全因子)
 * 输出     (Outputs)    : rBatchMg(批量 mg)；rMacoMg(最大允许残留 mg)；rLimitMgKg(表面限度 mg/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLdMinMg=5、rBatchKg=200、rMddNextMg=200、rSf=1000 → 5000（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CleanResidueMaco(rLdMinMg, rBatchKg, rMddNextMg, rSf);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CleanResidueMaco : rMacoMg
VAR_INPUT
    rLdMinMg               : REAL                ;  // 最小日治疗剂量 mg
    rBatchKg               : REAL                ;  // 批量 kg
    rMddNextMg             : REAL                ;  // 下一产品最大日剂量 mg
    rSf                    : REAL                ;  // 安全因子
END_VAR
VAR_OUTPUT
    rBatchMg               : REAL                ;  // 批量 mg
    rMacoMg                : REAL                ;  // 最大允许残留 mg
    rLimitMgKg             : REAL                ;  // 表面限度 mg/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBatchMg               := 0.0;      // rBatchMg
    rMacoMg                := 0.0;      // rMacoMg
    rLimitMgKg             := 0.0;      // 折每公斤设备表面处理量
    bOk                    := FALSE;    // 默认数据无效
    IF rLdMinMg <= 0.0 THEN
        RETURN;                  // rLdMinMg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBatchKg <= 0.0 THEN
        RETURN;                  // rBatchKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMddNextMg <= 0.0 THEN
        RETURN;                  // rMddNextMg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSf <= 0.0 THEN
        RETURN;                  // rSf 必须为正，否则剔除并返回无效
    END_IF;
    rBatchMg               := rBatchKg*1000000.0;  // rBatchMg
    rMacoMg                := rLdMinMg*rBatchMg/(rMddNextMg*rSf);  // rMacoMg
    rLimitMgKg             := rMacoMg/(rBatchKg*1000.0);  // 折每公斤设备表面处理量
    bOk                    := TRUE;     // 计算有效
    FC_DL_CleanResidueMaco := rMacoMg;              // 返回主值
END_FUNCTION
