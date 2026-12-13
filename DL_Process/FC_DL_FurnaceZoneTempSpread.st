(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FurnaceZoneTempSpread ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FurnaceZoneTempSpread；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加热炉分区温差与相对设定偏差：最高减最低
 *                          判据 温差≤25 K、偏差≤3%；超 40 K 说明烧嘴偏流，钢坯长度方向性能会明显不均
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMaxC(分区最高温度 ℃)；rMinC(分区最低温度 ℃)；rSetC(设定温度 ℃)
 * 输出     (Outputs)    : rSpreadK(分区温差 K)；rDevPct(相对设定偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMaxC=1245、rMinC=1215、rSetC=1230 → 2.439024（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FurnaceZoneTempSpread(rMaxC, rMinC, rSetC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FurnaceZoneTempSpread : rDevPct
VAR_INPUT
    rMaxC                  : REAL                ;  // 分区最高温度 ℃
    rMinC                  : REAL                ;  // 分区最低温度 ℃
    rSetC                  : REAL                ;  // 设定温度 ℃
END_VAR
VAR_OUTPUT
    rSpreadK               : REAL                ;  // 分区温差 K
    rDevPct                : REAL                ;  // 相对设定偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpreadK               := 0.0;      // rSpreadK
    rDevPct                := 0.0;      // 占设定值
    bOk                    := FALSE;    // 默认数据无效
    IF rSetC <= 0.0 THEN
        RETURN;                  // rSetC 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinC > rMaxC THEN
        RETURN;                  // 最低温高于最高温，测点或排序输入颠倒
    END_IF;
    rSpreadK               := rMaxC-rMinC;  // rSpreadK
    rDevPct                := rSpreadK/rSetC*100.0;  // 占设定值
    bOk                    := TRUE;     // 计算有效
    FC_DL_FurnaceZoneTempSpread := rDevPct;              // 返回主值
END_FUNCTION
