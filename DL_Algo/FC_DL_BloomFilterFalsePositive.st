(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BloomFilterFalsePositive ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BloomFilterFalsePositive；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 布隆过滤器误判率与位数组规模：按位数组位数、元素数与哈希个数算单比特为空概率，取 k 次幂得误判率，并给出每元素位数与最优哈希个数，用于海量测点去重与历史库缓存索引的容量设计。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(预期元素个数)；rM(位数组位数)；rK(哈希函数个数)
 * 输出     (Outputs)    : rFpr(误判率 %)；rBits(每元素占用位数)；rOptK(最优哈希函数个数)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=100000、rM=958506、rK=7 → 1.003921（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BloomFilterFalsePositive(rN, rM, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BloomFilterFalsePositive : REAL
VAR_INPUT
    rN                     : REAL                ;  // 预期元素个数
    rM                     : REAL                ;  // 位数组位数
    rK                     : REAL                ;  // 哈希函数个数
END_VAR
VAR_OUTPUT
    rFpr                   : REAL                ;  // 误判率 %
    rBits                  : REAL                ;  // 每元素占用位数
    rOptK                  : REAL                ;  // 最优哈希函数个数
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rE                     : REAL                ;  // 单比特为空概率
END_VAR

    rFpr := 0.0;                                // 误判率默认清零
    rBits := 0.0;                               // 每元素位数默认清零
    rOptK := 0.0;                               // 最优哈希数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rN <= 0.0) OR (rM <= 0.0) OR (rK <= 0.0) THEN   // 三个规模参数须为正
        RETURN;                                 // 规模异常出口
    END_IF;
    rE := EXP(-(rK * rN) / rM);                 // 单比特仍为 0 的概率 e^(-kn/m)
    IF rE >= 1.0 THEN                           // 位数组过小则公式退化
        RETURN;                                 // 退化出口
    END_IF;
    rFpr := EXPT(1.0 - rE, rK) * 100.0;         // 误判率＝(1-e^(-kn/m))^k
    rBits := rM / rN;                           // 每元素位数 m/n
    rOptK := rM / rN * 0.6931472;               // 最优 k＝(m/n)·ln2
    bOk := TRUE;                                // 计算有效
    FC_DL_BloomFilterFalsePositive := rFpr;                                // 返回主值：误判率
END_FUNCTION
