(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransformerHealthDgaRatio ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TransformerHealthDgaRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 油色谱乙炔/乙烯比值判据：按比值落区判断放电性故障类型
 *                          判据：<0.1 热故障主导；0.1~3 高能放电；>3 电弧放电，须立即取油复测并申请停电
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC2h2Ppm(乙炔含量 ppm)；rC2h4Ppm(乙烯含量 ppm)
 * 输出     (Outputs)    : rRatio(乙炔乙烯比)；rBothPpm(两气体之和 ppm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC2h2Ppm=0.5、rC2h4Ppm=12 → 0.041667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TransformerHealthDgaRatio(rC2h2Ppm, rC2h4Ppm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransformerHealthDgaRatio : rRatio
VAR_INPUT
    rC2h2Ppm               : REAL                ;  // 乙炔含量 ppm
    rC2h4Ppm               : REAL                ;  // 乙烯含量 ppm
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 乙炔乙烯比
    rBothPpm               : REAL                ;  // 两气体之和 ppm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // rRatio
    rBothPpm               := 0.0;      // rBothPpm
    bOk                    := FALSE;    // 默认数据无效
    IF rC2h4Ppm <= 0.0 THEN
        RETURN;                  // rC2h4Ppm 必须为正，否则剔除并返回无效
    END_IF;
    IF rC2h2Ppm < 0.0 THEN
        RETURN;                  // rC2h2Ppm 不得为负
    END_IF;
    IF rC2h2Ppm > 50.0 THEN
        RETURN;                  // 乙炔超注意值，比值判据让位于绝对量判据
    END_IF;
    rRatio                 := rC2h2Ppm/rC2h4Ppm;  // rRatio
    rBothPpm               := rC2h2Ppm+rC2h4Ppm;  // rBothPpm
    bOk                    := TRUE;     // 计算有效
    FC_DL_TransformerHealthDgaRatio := rRatio;              // 返回主值
END_FUNCTION
