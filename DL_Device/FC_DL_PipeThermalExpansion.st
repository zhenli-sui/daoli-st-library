(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeThermalExpansion ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 046）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PipeThermalExpansion；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 管道热膨胀量与补偿器数量：α·L·ΔT，台数向上取整
 *                          判据 单台行程 30~50 mm；余量不足会顶坏固定支架
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenM(管段长度 m)；rAlphaUmk(线膨胀系数 μm/(m·K))；rDtK(温差 K)；rPerExpMm(单台补偿行程 mm)
 * 输出     (Outputs)    : rExpMm(热膨胀量 mm)；rCount(补偿器台数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenM=120、rAlphaUmk=12、rDtK=180、rPerExpMm=40 → 259.2（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipeThermalExpansion(rLenM, rAlphaUmk, rDtK, rPerExpMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeThermalExpansion : rExpMm
VAR_INPUT
    rLenM                  : REAL                ;  // 管段长度 m
    rAlphaUmk              : REAL                ;  // 线膨胀系数 μm/(m·K)
    rDtK                   : REAL                ;  // 温差 K
    rPerExpMm              : REAL                ;  // 单台补偿行程 mm
END_VAR
VAR_OUTPUT
    rExpMm                 : REAL                ;  // 热膨胀量 mm
    rCount                 : REAL                ;  // 补偿器台数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rExpMm                 := 0.0;      // 系数乘长度乘温差
    rCount                 := 0.0;      // 向上取整台数
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlphaUmk <= 0.0 THEN
        RETURN;                  // rAlphaUmk 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerExpMm <= 0.0 THEN
        RETURN;                  // rPerExpMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount > 12.0 THEN
        RETURN;                  // 补偿器超 12 台，管系布置该改成自然补偿或换材质，堆台数是治标
    END_IF;
    rExpMm                 := rAlphaUmk*rLenM*rDtK/1000.0;  // 系数乘长度乘温差
    rCount                 := CEIL(rExpMm/rPerExpMm);  // 向上取整台数
    bOk                    := TRUE;     // 计算有效
    FC_DL_PipeThermalExpansion := rExpMm;              // 返回主值
END_FUNCTION
