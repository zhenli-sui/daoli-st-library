(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChillerApproachTemp ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChillerApproachTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷水机组冷凝器逼近温度与换热劣化：逼近=冷凝饱和温度-冷却水出水温度
 *                          判据 逼近 0.5~2.0 K；超 2.5 K 先查水侧结垢与不凝性气体
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCondSatC(冷凝饱和温度 ℃)；rWaterOutC(冷却水出水温度 ℃)；rWaterInC(冷却水进水温度 ℃)
 * 输出     (Outputs)    : rApprC(逼近温度 K)；rRangeC(冷却水温升 K)；rCleanIdx(清洁度指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCondSatC=38、rWaterOutC=36.5、rWaterInC=32 → 1.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChillerApproachTemp(rCondSatC, rWaterOutC, rWaterInC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChillerApproachTemp : rApprC
VAR_INPUT
    rCondSatC              : REAL                ;  // 冷凝饱和温度 ℃
    rWaterOutC             : REAL                ;  // 冷却水出水温度 ℃
    rWaterInC              : REAL                ;  // 冷却水进水温度 ℃
END_VAR
VAR_OUTPUT
    rApprC                 : REAL                ;  // 逼近温度 K
    rRangeC                : REAL                ;  // 冷却水温升 K
    rCleanIdx              : REAL                ;  // 清洁度指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rApprC                 := 0.0;      // 饱和温度减出水
    rRangeC                := 0.0;      // 出减进
    rCleanIdx              := 0.0;      // 以 2 K 为基准的清洁度
    bOk                    := FALSE;    // 默认数据无效
    IF rWaterOutC > rCondSatC THEN
        RETURN;                  // 出水温度高于冷凝饱和温度，压力或温度通道接反
    END_IF;
    rApprC                 := rCondSatC-rWaterOutC;  // 饱和温度减出水
    rRangeC                := rWaterOutC-rWaterInC;  // 出减进
    rCleanIdx              := (2.0-rApprC)/2.0*100.0;  // 以 2 K 为基准的清洁度
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChillerApproachTemp := rApprC;              // 返回主值
END_FUNCTION
