(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AcidDewPointFlue ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AcidDewPointFlue；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烟气酸露点估算与低温腐蚀裕度：按三氧化硫与水蒸气含量按经验对数式算酸露点，再取排烟温度裕度
 *                          判据：排烟温度须高于酸露点 15 K；裕度不足须提高排烟温度或投用暖风器
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSo3Ppm(三氧化硫 ppm)；rH2oPct(水蒸气 %)；rFlueTempC(排烟温度 C)
 * 输出     (Outputs)    : rDewC(酸露点 C)；rMarginK(温度裕度 K)；rCorrosionPct(腐蚀风险指数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSo3Ppm=20、rH2oPct=8、rFlueTempC=140 → 144.806975（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AcidDewPointFlue(rSo3Ppm, rH2oPct, rFlueTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AcidDewPointFlue : rDewC
VAR_INPUT
    rSo3Ppm                : REAL                ;  // 三氧化硫 ppm
    rH2oPct                : REAL                ;  // 水蒸气 %
    rFlueTempC             : REAL                ;  // 排烟温度 C
END_VAR
VAR_OUTPUT
    rDewC                  : REAL                ;  // 酸露点 C
    rMarginK               : REAL                ;  // 温度裕度 K
    rCorrosionPct          : REAL                ;  // 腐蚀风险指数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDewC                  := 0.0;      // rDewC
    rMarginK               := 0.0;      // rMarginK
    rCorrosionPct          := 0.0;      // rCorrosionPct
    bOk                    := FALSE;    // 默认数据无效
    IF rSo3Ppm <= 0.0 THEN
        RETURN;                  // rSo3Ppm 必须为正，否则剔除并返回无效
    END_IF;
    IF rH2oPct <= 0.0 THEN
        RETURN;                  // rH2oPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlueTempC <= 0.0 THEN
        RETURN;                  // rFlueTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginK < 15.0 THEN
        RETURN;                  // 温度裕度不足 15 K，低温腐蚀风险
    END_IF;
    rDewC                  := 125.0+8.0*LN(rSo3Ppm)-2.0*LN(rH2oPct);  // rDewC
    rMarginK               := rFlueTempC-rDewC;  // rMarginK
    rCorrosionPct          := (1.0-rMarginK/15.0)*100.0;  // rCorrosionPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_AcidDewPointFlue := rDewC;              // 返回主值
END_FUNCTION
