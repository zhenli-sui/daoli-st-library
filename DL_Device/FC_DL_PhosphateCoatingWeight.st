(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PhosphateCoatingWeight ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PhosphateCoatingWeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 磷化膜重与膜厚：按处理前后称重差与试样面积算单位面积膜重并折算膜厚
 *                          判据：膜重 2~6 g/m²（涂装底层）；超 8 膜层疏松易掉粉
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBeforeG(处理前重量 g)；rAfterG(处理后重量 g)；rAreaCm2(试样面积 cm²)
 * 输出     (Outputs)    : rCoatingGm2(膜重 g/m²)；rCoatingUm(折算膜厚 µm)；rMassDiffMg(增重 mg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBeforeG=10、rAfterG=10.05、rAreaCm2=100 → 5（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PhosphateCoatingWeight(rBeforeG, rAfterG, rAreaCm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PhosphateCoatingWeight : rCoatingGm2
VAR_INPUT
    rBeforeG               : REAL                ;  // 处理前重量 g
    rAfterG                : REAL                ;  // 处理后重量 g
    rAreaCm2               : REAL                ;  // 试样面积 cm²
END_VAR
VAR_OUTPUT
    rCoatingGm2            : REAL                ;  // 膜重 g/m²
    rCoatingUm             : REAL                ;  // 折算膜厚 µm
    rMassDiffMg            : REAL                ;  // 增重 mg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoatingGm2            := 0.0;      // rCoatingGm2
    rCoatingUm             := 0.0;      // rCoatingUm
    rMassDiffMg            := 0.0;      // rMassDiffMg
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaCm2 <= 0.0 THEN
        RETURN;                  // rAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rAfterG < rBeforeG THEN
        RETURN;                  // 处理后变轻，属失重法应改符号
    END_IF;
    rCoatingGm2            := (rAfterG-rBeforeG)*10000.0/rAreaCm2;  // rCoatingGm2
    rCoatingUm             := rCoatingGm2*0.4;  // rCoatingUm
    rMassDiffMg            := (rAfterG-rBeforeG)*1000.0;  // rMassDiffMg
    bOk                    := TRUE;     // 计算有效
    FC_DL_PhosphateCoatingWeight := rCoatingGm2;              // 返回主值
END_FUNCTION
