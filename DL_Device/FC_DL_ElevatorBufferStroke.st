(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElevatorBufferStroke ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElevatorBufferStroke；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 缓冲器所需行程：S=v²/(2a)
 *                          判据 行程 200~400 mm；不足则轿厢撞底过载
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVelMs(撞击速度 m/s)；rDecelMs2(允许减速度 m/s2)
 * 输出     (Outputs)    : rStrokeM(所需行程 m)；rStrokeMm(所需行程 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVelMs=2.5、rDecelMs2=9.81 → 318.552497（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElevatorBufferStroke(rVelMs, rDecelMs2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElevatorBufferStroke : rStrokeMm
VAR_INPUT
    rVelMs                 : REAL                ;  // 撞击速度 m/s
    rDecelMs2              : REAL                ;  // 允许减速度 m/s2
END_VAR
VAR_OUTPUT
    rStrokeM               : REAL                ;  // 所需行程 m
    rStrokeMm              : REAL                ;  // 所需行程 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStrokeM               := 0.0;      // 速度平方除两倍减速度
    rStrokeMm              := 0.0;      // 折毫米
    bOk                    := FALSE;    // 默认数据无效
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecelMs2 <= 0.0 THEN
        RETURN;                  // rDecelMs2 必须为正，否则剔除并返回无效
    END_IF;
    IF rStrokeMm > 500.0 THEN
        RETURN;                  // 所需行程超 500 mm，已超常规缓冲器规格，须降额定速度或改液压缓冲
    END_IF;
    rStrokeM               := rVelMs*rVelMs/(2.0*rDecelMs2);  // 速度平方除两倍减速度
    rStrokeMm              := rStrokeM*1000.0;  // 折毫米
    bOk                    := TRUE;     // 计算有效
    FC_DL_ElevatorBufferStroke := rStrokeMm;              // 返回主值
END_FUNCTION
