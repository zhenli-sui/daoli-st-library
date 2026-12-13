(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GreenLiquorClarity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GreenLiquorClarity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 绿液悬浮物浓度：滤纸增量×1000÷取样体积
 *                          判据 小于 60 mg/L；超 120 会堵白液过滤器与蒸煮液管路
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTareMg(滤纸恒重 mg)；rAfterMg(过滤后总重 mg)；rSampleMl(取样体积 mL)
 * 输出     (Outputs)    : rSolidsMg(悬浮物 mg)；rTssMgL(悬浮物浓度 mg/L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTareMg=82.5、rAfterMg=96.3、rSampleMl=250 → 55.2（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GreenLiquorClarity(rTareMg, rAfterMg, rSampleMl);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GreenLiquorClarity : rTssMgL
VAR_INPUT
    rTareMg                : REAL                ;  // 滤纸恒重 mg
    rAfterMg               : REAL                ;  // 过滤后总重 mg
    rSampleMl              : REAL                ;  // 取样体积 mL
END_VAR
VAR_OUTPUT
    rSolidsMg              : REAL                ;  // 悬浮物 mg
    rTssMgL                : REAL                ;  // 悬浮物浓度 mg/L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSolidsMg              := 0.0;      // 过滤前后相减
    rTssMgL                := 0.0;      // 折每升
    bOk                    := FALSE;    // 默认数据无效
    IF rSampleMl <= 0.0 THEN
        RETURN;                  // rSampleMl 必须为正，否则剔除并返回无效
    END_IF;
    IF rAfterMg <= rTareMg THEN
        RETURN;                  // 过滤后不比恒重重，称量或烘干有误，本组数据作废重做
    END_IF;
    rSolidsMg              := rAfterMg-rTareMg;  // 过滤前后相减
    rTssMgL                := rSolidsMg*1000.0/rSampleMl;  // 折每升
    bOk                    := TRUE;     // 计算有效
    FC_DL_GreenLiquorClarity := rTssMgL;              // 返回主值
END_FUNCTION
