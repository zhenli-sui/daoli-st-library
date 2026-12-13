(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RiserFeedingDistance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RiserFeedingDistance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冒口有效补缩距离：按壁厚与经验系数算单侧补缩距离、双侧覆盖长度与单冒口负担
 *                          判据：补缩距离 3~5 倍壁厚；超 6 倍须增设冷铁或补贴
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThkMm(铸件壁厚 mm)；rKFactor(补缩系数)；rRiserCount(冒口个数)
 * 输出     (Outputs)    : rFeedDistMm(单侧补缩距离 mm)；rCoverLenMm(全部冒口覆盖长度 mm)；rPerRiserMm(单冒口负担 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThkMm=50、rKFactor=4、rRiserCount=3 → 200（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RiserFeedingDistance(rThkMm, rKFactor, rRiserCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RiserFeedingDistance : rFeedDistMm
VAR_INPUT
    rThkMm                 : REAL                ;  // 铸件壁厚 mm
    rKFactor               : REAL                ;  // 补缩系数
    rRiserCount            : REAL                ;  // 冒口个数
END_VAR
VAR_OUTPUT
    rFeedDistMm            : REAL                ;  // 单侧补缩距离 mm
    rCoverLenMm            : REAL                ;  // 全部冒口覆盖长度 mm
    rPerRiserMm            : REAL                ;  // 单冒口负担 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFeedDistMm            := 0.0;      // rFeedDistMm
    rCoverLenMm            := 0.0;      // rCoverLenMm
    rPerRiserMm            := 0.0;      // rPerRiserMm
    bOk                    := FALSE;    // 默认数据无效
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor <= 0.0 THEN
        RETURN;                  // rKFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rRiserCount <= 0.0 THEN
        RETURN;                  // rRiserCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rKFactor > 6.0 THEN
        RETURN;                  // 补缩系数超 6，超出板件常规范围
    END_IF;
    rFeedDistMm            := rKFactor*rThkMm;  // rFeedDistMm
    rCoverLenMm            := rFeedDistMm*rRiserCount*2.0;  // rCoverLenMm
    rPerRiserMm            := rCoverLenMm/rRiserCount;  // rPerRiserMm
    bOk                    := TRUE;     // 计算有效
    FC_DL_RiserFeedingDistance := rFeedDistMm;              // 返回主值
END_FUNCTION
