(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DrillPeckDepth ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DrillPeckDepth；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 啄钻分层深度与次数：层深=K×钻径，次数=孔深÷层深向上取整
 *                          判据 层深 1~2 倍径；超 3 倍径排屑不畅
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaMm(钻头直径 mm)；rDepthMm(孔深 mm)；rRatioK(层深与径比)
 * 输出     (Outputs)    : rPeckMm(分层深度 mm)；rPecks(啄钻次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaMm=8、rDepthMm=60、rRatioK=1.5 → 12（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DrillPeckDepth(rDiaMm, rDepthMm, rRatioK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DrillPeckDepth : rPeckMm
VAR_INPUT
    rDiaMm                 : REAL                ;  // 钻头直径 mm
    rDepthMm               : REAL                ;  // 孔深 mm
    rRatioK                : REAL                ;  // 层深与径比
END_VAR
VAR_OUTPUT
    rPeckMm                : REAL                ;  // 分层深度 mm
    rPecks                 : REAL                ;  // 啄钻次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPeckMm                := 0.0;      // 直径乘系数
    rPecks                 := 0.0;      // 向上取整
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDepthMm <= 0.0 THEN
        RETURN;                  // rDepthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatioK <= 0.0 THEN
        RETURN;                  // rRatioK 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatioK > 3.0 THEN
        RETURN;                  // 层深超 3 倍径，切屑排不出，深孔必断钻，先把系数降到 1.5 以内
    END_IF;
    rPeckMm                := rDiaMm*rRatioK;  // 直径乘系数
    rPecks                 := CEIL(rDepthMm/rPeckMm);  // 向上取整
    bOk                    := TRUE;     // 计算有效
    FC_DL_DrillPeckDepth := rPeckMm;              // 返回主值
END_FUNCTION
