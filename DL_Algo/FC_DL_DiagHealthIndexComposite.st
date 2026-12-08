(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagHealthIndexComposite
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   设备健康指数合成：多子指标加权归一为 0~100 分。
 *   每个子指标给出实测值与劣化上下限，先归一为 0~100 的健康分，再按权重加权。
 *   缺失子指标（权重填 0）不参与，权重按实际参与项重新归一——
 *   否则缺一个指标就会把总分整体压低，造成「越缺数据越差」的假象。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 13374 状态监测与诊断数据处理框架中健康评估层的一般做法
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 四个子指标各 0..100 分或原始值+限值；权重 0..10；输出 0..100
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rSub1              : REAL   ｜ 子指标 1 实测值
// [IN  ] rSub2              : REAL   ｜ 子指标 2 实测值
// [IN  ] rSub3              : REAL   ｜ 子指标 3 实测值
// [IN  ] rSub4              : REAL   ｜ 子指标 4 实测值
// [IN  ] rBadLimit          : REAL   ｜ 劣化上限（达到即 0 分）
// [IN  ] rGoodLimit         : REAL   ｜ 良好上限（不超即 100 分）
// [IN  ] rW1                : REAL   ｜ 权重 1
// [IN  ] rW2                : REAL   ｜ 权重 2
// [IN  ] rW3                : REAL   ｜ 权重 3
// [IN  ] rW4                : REAL   ｜ 权重 4
// [OUT ] rHealth            : REAL   ｜ 综合健康指数 0..100
// [OUT ] rWeightSum         : REAL   ｜ 实际参与权重和
// [OUT ] nUsed              : INT    ｜ 参与项数
// [OUT ] nGrade             : INT    ｜ 0 良好/1 注意/2 警告/3 严重
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: score_i = 100*(bad - v)/(bad - good) clamp 0..100；HI = Σw_i*score_i / Σw_i
// 调用示例 / usage:
//   bOk := FC_DL_DiagHealthIndexComposite(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagHealthIndexComposite : BOOL
VAR_INPUT
    rSub1          : REAL   ;  // 子指标 1 实测值
    rSub2          : REAL   ;  // 子指标 2 实测值
    rSub3          : REAL   ;  // 子指标 3 实测值
    rSub4          : REAL   ;  // 子指标 4 实测值
    rBadLimit      : REAL   ;  // 劣化上限（达到即 0 分）
    rGoodLimit     : REAL   ;  // 良好上限（不超即 100 分）
    rW1            : REAL   ;  // 权重 1
    rW2            : REAL   ;  // 权重 2
    rW3            : REAL   ;  // 权重 3
    rW4            : REAL   ;  // 权重 4

END_VAR
VAR_OUTPUT
    rHealth        : REAL   ;  // 综合健康指数 0..100
    rWeightSum     : REAL   ;  // 实际参与权重和
    nUsed          : INT    ;  // 参与项数
    nGrade         : INT    ;  // 0 良好/1 注意/2 警告/3 严重
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rS             : REAL   ;  // 归一分子
    rAcc           : REAL   ;  // 加权累加
    i              : INT    ;  // 循环
    rV             : REAL   ;  // 当前子指标
    rW             : REAL   ;  // 当前权重
END_VAR
VAR CONSTANT
    DL_HI_MAX            : REAL   := 100.0      ;  // 满分
    DL_G1                : REAL   := 80.0       ;  // 注意阈值
    DL_G2                : REAL   := 60.0       ;  // 警告阈值
    DL_G3                : REAL   := 40.0       ;  // 严重阈值

END_VAR
    bOk := FALSE;
    rHealth := 0.0;
    rWeightSum := 0.0;
    rAcc := 0.0;
    nUsed := 0;
    nGrade := 0;

    // 限值必须 good < bad，否则归一化分母为负，分数方向会反
    IF rBadLimit <= rGoodLimit THEN
        RETURN;
    END_IF;

    // 逐项归一 + 加权；权重为 0 的项视为缺失，直接跳过
    FOR i := 1 TO 4 DO
        CASE i OF
            1: rV := rSub1; rW := rW1;
            2: rV := rSub2; rW := rW2;
            3: rV := rSub3; rW := rW3;
            4: rV := rSub4; rW := rW4;
        ELSE
            rV := 0.0; rW := 0.0;
        END_CASE;

        IF rW > 0.0 THEN
            // 线性归一：良好限值得满分，劣化限值得 0 分
            rS := DL_HI_MAX * (rBadLimit - rV) / (rBadLimit - rGoodLimit);
            IF rS > DL_HI_MAX THEN
                rS := DL_HI_MAX;      // 优于良好限值仍按满分封顶
            END_IF;
            IF rS < 0.0 THEN
                rS := 0.0;            // 劣于劣化限值按 0 分封底
            END_IF;
            rAcc := rAcc + rW * rS;
            rWeightSum := rWeightSum + rW;
            nUsed := nUsed + 1;
        END_IF;
    END_FOR;

    // 全部权重为零说明没有可用数据，此时不能给 0 分（会被误读为严重劣化）
    IF rWeightSum <= 0.0 THEN
        rHealth := 0.0;
        nGrade := 3;
        RETURN;
    END_IF;

    rHealth := rAcc / rWeightSum;

    // 四级判定
    IF rHealth >= DL_G1 THEN
        nGrade := 0;
    ELSIF rHealth >= DL_G2 THEN
        nGrade := 1;
    ELSIF rHealth >= DL_G3 THEN
        nGrade := 2;
    ELSE
        nGrade := 3;
    END_IF;

    bOk := TRUE;
    FC_DL_DiagHealthIndexComposite := bOk;
END_FUNCTION
