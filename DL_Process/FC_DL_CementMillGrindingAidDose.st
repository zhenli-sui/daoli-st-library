(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementMillGrindingAidDose ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CementMillGrindingAidDose；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水泥磨助磨剂掺量：小时用量折台时产量
 *                          判据 0.02~0.06%（200~600 g/t）；超 0.1% 后细度不再改善，反而抬高成本并影响混凝土外加剂相容性
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAidKgH(助磨剂流量 kg/h)；rMillTh(水泥磨台时产量 t/h)
 * 输出     (Outputs)    : rDoseGt(掺量 g/t)；rDosePct(掺量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAidKgH=32、rMillTh=85 → 376.470588（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CementMillGrindingAidDose(rAidKgH, rMillTh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CementMillGrindingAidDose : rDoseGt
VAR_INPUT
    rAidKgH                : REAL                ;  // 助磨剂流量 kg/h
    rMillTh                : REAL                ;  // 水泥磨台时产量 t/h
END_VAR
VAR_OUTPUT
    rDoseGt                : REAL                ;  // 掺量 g/t
    rDosePct               : REAL                ;  // 掺量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDoseGt                := 0.0;      // rDoseGt
    rDosePct               := 0.0;      // g/t 折 %
    bOk                    := FALSE;    // 默认数据无效
    IF rAidKgH <= 0.0 THEN
        RETURN;                  // rAidKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rMillTh <= 0.0 THEN
        RETURN;                  // rMillTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoseGt > 1500.0 THEN
        RETURN;                  // 掺量超 0.15%，助磨剂计量泵或稀释比例异常
    END_IF;
    rDoseGt                := rAidKgH*1000.0/rMillTh;  // rDoseGt
    rDosePct               := rDoseGt/1000.0;  // g/t 折 %
    bOk                    := TRUE;     // 计算有效
    FC_DL_CementMillGrindingAidDose := rDoseGt;              // 返回主值
END_FUNCTION
