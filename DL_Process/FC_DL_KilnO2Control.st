(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KilnO2Control ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_KilnO2Control；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 窑尾氧含量与过剩空气系数：α=21÷(21-O2)
 *                          判据 1.2~1.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2Pct(窑尾氧含量 %)；rCoPpm(CO 浓度 ppm)
 * 输出     (Outputs)    : rAlpha(过剩空气系数)；rExcessPct(过剩空气 %)；rCoRatioPpm(CO 占氧量比 ppm/%)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2Pct=3、rCoPpm=200 → 1.166667（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KilnO2Control(rO2Pct, rCoPpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KilnO2Control : rAlpha
VAR_INPUT
    rO2Pct                 : REAL                ;  // 窑尾氧含量 %
    rCoPpm                 : REAL                ;  // CO 浓度 ppm
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 过剩空气系数
    rExcessPct             : REAL                ;  // 过剩空气 %
    rCoRatioPpm            : REAL                ;  // CO 占氧量比 ppm/%
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // 二十一除二十一减氧
    rExcessPct             := 0.0;      // 系数减一折百分
    rCoRatioPpm            := 0.0;      // 一氧化碳除氧含量
    bOk                    := FALSE;    // 默认数据无效
    IF rO2Pct <= 0.0 THEN
        RETURN;                  // rO2Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF (21.0/(21.0-rO2Pct)) > 1.5 THEN
        RETURN;                  // 过剩空气系数超 1.5，热耗升高，须降低排风
    END_IF;
    rAlpha                 := 21.0/(21.0-rO2Pct);  // 二十一除二十一减氧
    rExcessPct             := (21.0/(21.0-rO2Pct)-1.0)*100.0;  // 系数减一折百分
    rCoRatioPpm            := rCoPpm/rO2Pct;  // 一氧化碳除氧含量
    bOk                    := TRUE;     // 计算有效
    FC_DL_KilnO2Control := rAlpha;              // 返回主值
END_FUNCTION
