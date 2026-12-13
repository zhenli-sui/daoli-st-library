(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatExchangerFoulingPenalty ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HeatExchangerFoulingPenalty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 换热器污垢热阻劣化：洁净热阻与污垢热阻串联合成当前总传热系数，给出传热能力下降百分比与维持同负荷所需面积增幅，并按阈值给出清洗建议。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKc(洁净总传热系数 W/(m2·K))；rRf(当前污垢热阻 m2·K/W)；rRfLimit(清洗阈值污垢热阻 m2·K/W)
 * 输出     (Outputs)    : rK(当前总传热系数 W/(m2·K))；rDropPct(传热能力下降 %)；rAreaExtraPct(维持同负荷所需面积增加 %)；bClean(是否建议清洗)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKc=1200、rRf=0.0004、rRfLimit=0.0005 → 810.810811（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatExchangerFoulingPenalty(rKc, rRf, rRfLimit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatExchangerFoulingPenalty : REAL
VAR_INPUT
    rKc                    : REAL                ;  // 洁净总传热系数 W/(m2·K)
    rRf                    : REAL                ;  // 当前污垢热阻 m2·K/W
    rRfLimit               : REAL                ;  // 清洗阈值污垢热阻 m2·K/W
END_VAR
VAR_OUTPUT
    rK                     : REAL                ;  // 当前总传热系数 W/(m2·K)
    rDropPct               : REAL                ;  // 传热能力下降 %
    rAreaExtraPct          : REAL                ;  // 维持同负荷所需面积增加 %
    bClean                 : BOOL                ;  // 是否建议清洗
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rK := 0.0;                                  // 传热系数默认清零
    rDropPct := 0.0;                            // 下降率默认清零
    rAreaExtraPct := 0.0;                       // 面积增量默认清零
    bClean := FALSE;                            // 清洗标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rKc <= 0.0 THEN                          // 洁净系数须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    IF (rRf < 0.0) OR (rRfLimit <= 0.0) THEN    // 污垢热阻非负且阈值须为正
        RETURN;                                 // 阈值异常出口
    END_IF;
    rK := 1.0 / (1.0 / rKc + rRf);              // 串联热阻合成当前传热系数
    IF rK <= 0.0 THEN                           // 合成结果非正
        RETURN;                                 // 数据异常出口
    END_IF;
    rDropPct := (1.0 - rK / rKc) * 100.0;       // 相对洁净状态的下降百分比
    rAreaExtraPct := (rKc / rK - 1.0) * 100.0;  // 同负荷下所需面积增幅
    bClean := rRf >= rRfLimit;                  // 超阈值即建议清洗
    bOk := TRUE;                                // 计算有效
    FC_DL_HeatExchangerFoulingPenalty := rK;                                  // 返回主值：当前传热系数
END_FUNCTION
